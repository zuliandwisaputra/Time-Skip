import '../rendering/runner_motion_art.dart';
import '../rendering/soft_sprites.dart';
import '../world/render_view.dart';
import '../../../presentation/runner_avatar.dart';
import '../systems/runner_session.dart';
import '../../../models/character_config.dart';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../models/era_type.dart';
import '../models/run_state.dart';
import '../systems/runner_movement.dart';
import '../world/depth_presented.dart';
import '../world/runner_projection.dart';

/// Two sprite frames blended by [mix] plus a body transform about the feet.
class _Pose {
  int from = 0, to = 0;
  double mix = 0, lift = 0, roll = 0, scaleX = 1, scaleY = 1;
  void set(int a, [int? b, double t = 0]) {
    from = a;
    to = b ?? a;
    mix = b == null ? 0 : t.clamp(0.0, 1.0);
  }
}

class _Dust {
  double x = 0, y = 0, vx = 0, vy = 0, age = 0, life = 0, size = 0;
  bool get alive => age < life;
}

class PlayerComponent extends PositionComponent
    with HasGameReference, DepthPresented {
  PlayerComponent(
    this.movement, {
    this.character = CharacterCatalog.kai,
    this.session,
  }) : super(anchor: Anchor.bottomCenter, priority: 10);

  final RunnerSession? session;
  @override
  double get presentedDistance => 0;
  @override
  bool get presentFog => false;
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

  /// Stride cycle in [0, 1); one cycle is two steps.
  double _cycle = 0;
  double _bank = 0;
  double _landing = 1, _slideExit = 1, _clock = 0;
  MovementState _lastState = MovementState.running;
  int _lastStep = 0;
  final _pose = _Pose();
  final List<_Dust> _dust = List.generate(28, (_) => _Dust());
  final _rng = math.Random(3);

  static const _landingTime = .2, _slideExitTime = .16;

  /// Projected body bounds; gameplay uses PlayerCollisionPose in world units.
  Rect get localHitbox => Rect.fromLTWH(
    size.x * (1 - movement.config.hitboxWidthFactor) / 2,
    0,
    size.x * movement.config.hitboxWidthFactor,
    size.y,
  );

  void resetVisual() {
    _stride = 0;
    _cycle = 0;
    _bank = 0;
    _landing = 1;
    _slideExit = 1;
    _lastState = movement.state;
    for (final d in _dust) {
      d.life = 0;
    }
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

  double get _standingPixels =>
      movement.config.standingHeight * size.y / movement.bodyHeight;

  @override
  void update(double dt) {
    super.update(dt);
    _stride = (_stride + dt * movement.runSpeed * 0.8) % (2 * math.pi);
    _clock += dt;
    // Cadence rises with speed but far slower than speed itself, as in a
    // real sprint where stride length does most of the work.
    final cadence = 1.25 + movement.runSpeed * .05;
    final direction = visualState == AvatarPose.rewind ? -1.0 : 1.0;
    _cycle = (_cycle + dt * cadence * direction) % 1;
    final state = movement.state;
    if (_lastState == MovementState.jumping && state != MovementState.jumping) {
      _landing = 0;
      _burst(9, 1.4);
    }
    if (_lastState == MovementState.sliding && state != MovementState.sliding) {
      _slideExit = 0;
    }
    if (_lastState != MovementState.sliding && state == MovementState.sliding) {
      _burst(6, 1.1);
    }
    _lastState = state;
    _landing = math.min(1, _landing + dt / _landingTime);
    _slideExit = math.min(1, _slideExit + dt / _slideExitTime);
    final bankTarget = (movement.targetLane - movement.lanePosition).clamp(
      -1.0,
      1.0,
    );
    _bank += (bankTarget - _bank) * (1 - math.exp(-dt * 14));
    // A puff each time a foot strikes the ground while running.
    final step = (_cycle * 2).floor();
    if (step != _lastStep && state == MovementState.running) {
      _burst(2, .55);
    }
    _lastStep = step;
    if (state == MovementState.sliding && _rng.nextDouble() < dt * 40) {
      _burst(1, .9);
    }
    for (final d in _dust) {
      if (!d.alive) continue;
      d.age += dt;
      d.x += d.vx * dt;
      d.y += d.vy * dt;
      d.vx *= 1 - dt * 2.5;
      d.vy *= 1 - dt * 1.5;
    }
    syncLayout(game.size);
  }

  void _burst(int count, double strength) {
    if (size.x <= 0) return;
    final unit = size.x / movement.config.playerWidth;
    for (var i = 0; i < count; i++) {
      final slot = _dust.firstWhere(
        (d) => !d.alive,
        orElse: () => _dust[_rng.nextInt(_dust.length)],
      );
      final side = _rng.nextDouble() * 2 - 1;
      slot
        ..x = side * unit * .18
        ..y = 0
        ..vx = side * unit * (.4 + _rng.nextDouble() * .8) * strength
        // Kicked back toward the camera: down the screen while growing.
        ..vy = unit * (.35 + _rng.nextDouble() * .6) * strength
        ..age = 0
        ..life = .35 + _rng.nextDouble() * .3
        ..size = unit * (.16 + _rng.nextDouble() * .14) * strength;
    }
  }

  void _resolvePose() {
    final p = _pose
      ..lift = 0
      ..roll = 0
      ..scaleX = 1
      ..scaleY = 1;
    final runFrame = _cycle * RunnerMotionArt.runFrames;
    final a = runFrame.floor() % RunnerMotionArt.runFrames;
    final b = (a + 1) % RunnerMotionArt.runFrames;
    final standing = _standingPixels;
    if (visualState == AvatarPose.hit) {
      p
        ..set(RunnerMotionArt.slide)
        ..roll = -.35
        ..scaleY = .92;
      return;
    }
    switch (movement.state) {
      case MovementState.jumping:
        final t = movement.jumpProgress;
        if (t < .1) {
          p.set(a, RunnerMotionArt.rise, _cut(t / .1));
          // Take-off: brief crouch, then the body extends upward.
          final squash = t < .04 ? -(t / .04) : (t - .04) / .06;
          p
            ..scaleY = 1 + .07 * squash
            ..scaleX = 1 - .035 * squash;
        } else if (t < .34) {
          p
            ..set(RunnerMotionArt.rise, RunnerMotionArt.tuck, (t - .1) / .24)
            ..scaleY = 1.05 - .05 * (t - .1) / .24;
        } else if (t < .64) {
          p.set(RunnerMotionArt.tuck);
        } else if (t < .82) {
          p.set(RunnerMotionArt.tuck, RunnerMotionArt.fall, (t - .64) / .18);
        } else {
          // Legs reach for the ground ahead of touchdown.
          p
            ..set(RunnerMotionArt.fall, RunnerMotionArt.idle, (t - .82) / .18)
            ..scaleY = 1 + .04 * (t - .82) / .18;
        }
      case MovementState.sliding:
        final t = 1 - movement.actionRemaining / movement.config.slideDuration;
        const enter = .1, exit = .9, crouch = .84;
        if (t < enter) {
          // Drop into the slide: squash first, swap pose half-way.
          final k = t / enter;
          p
            ..set(a, RunnerMotionArt.slide, _cut(k))
            ..scaleY = 1 - (1 - crouch) * k;
        } else if (t > exit) {
          final k = (t - exit) / (1 - exit);
          p
            ..set(RunnerMotionArt.slide)
            ..scaleY = crouch + (1 - crouch) * k * .6;
        } else {
          p
            ..set(RunnerMotionArt.slide)
            ..scaleY = crouch
            // Ground chatter while skidding.
            ..lift = math.sin(_clock * 63) * standing * .006;
        }
      case MovementState.running:
        p.set(a, b, _cycle * RunnerMotionArt.runFrames - runFrame.floor());
        // Two bounces per stride: highest in flight (frames 5 and 11).
        final u = (_cycle * 2) % 1;
        p
          ..lift = standing * .022 * (1 + math.cos(2 * math.pi * (u - .9)))
          ..roll = math.sin(2 * math.pi * _cycle) * .022
          ..scaleY = 1 - .018 * math.max(0, math.cos(2 * math.pi * (u - .4)));
        if (_slideExit < 1) {
          // Spring back up out of the slide.
          final k = _slideExit;
          p
            ..set(RunnerMotionArt.slide, a, _cut(k * 1.6))
            ..scaleY = .93 + .07 * k
            ..lift = 0;
        } else if (_landing < 1) {
          // Absorb the landing: knees bend, then the stride resumes.
          final k = _landing;
          final dip = math.sin(math.pi * k);
          p
            ..set(RunnerMotionArt.idle, a, _cut(k * 1.4))
            ..scaleY = 1 - .1 * dip
            ..scaleX = 1 + .05 * dip
            ..lift = 0;
        }
    }
    // Bank into lane changes around the feet.
    p.roll += _bank * .2;
  }

  /// Quick dissolve for very different poses: a long cross-fade between
  /// them would read as a double exposure.
  static double _cut(double k) {
    final t = ((k - .35) / .3).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  static final _bodyPaint = Paint()..filterQuality = FilterQuality.medium;
  static final _ghostPaint = Paint()..filterQuality = FilterQuality.medium;
  static final _shadowPaint = Paint()..filterQuality = FilterQuality.low;
  static final _dustPaint = Paint()..filterQuality = FilterQuality.low;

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
    final shadowScale = 1 - airborne * .3;
    final shadow = SoftSprites.shadow;
    final groundY = h + _screenElevation;
    if (shadow != null) {
      _shadowPaint.color = Color.fromRGBO(0, 0, 0, .55 - airborne * .25);
      canvas.drawImageRect(
        shadow,
        SoftSprites.shadowRect,
        Rect.fromCenter(
          center: Offset(w / 2, groundY - w * .02),
          width: w * (sliding ? 2.6 : 1.9) * shadowScale,
          height: w * .42 * shadowScale,
        ),
        _shadowPaint,
      );
    } else {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w / 2, groundY + 2),
          width: w * 1.5 * shadowScale,
          height: w * 0.3 * shadowScale,
        ),
        Paint()
          ..color = const Color(
            0xFF000000,
          ).withValues(alpha: .4 - airborne * .16),
      );
    }
    if (RunnerMotionArt.ready && RunnerMotionArt.supports(character.id)) {
      _renderSprite(canvas, w, h);
      _renderDust(canvas, w, groundY);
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

  void _renderSprite(Canvas canvas, double w, double h) {
    _resolvePose();
    final p = _pose;
    final scale = _standingPixels / RunnerMotionArt.bodyPixels;
    final id = character.id;
    // Light the runner with the era's ambient colour so it sits in the scene.
    final ambient = RenderView.atmosphere.ambient;
    _bodyPaint.colorFilter = ColorFilter.mode(ambient, BlendMode.modulate);
    void body(Paint paint, double opacity) {
      if (p.mix < 1) {
        paint.color = Color.fromRGBO(255, 255, 255, opacity);
        RunnerMotionArt.draw(canvas, id, p.from, scale, paint);
      }
      if (p.mix > 0) {
        paint.color = Color.fromRGBO(255, 255, 255, opacity * p.mix);
        RunnerMotionArt.draw(canvas, id, p.to, scale, paint);
      }
    }

    canvas.save();
    canvas.translate(w / 2, h - p.lift);
    canvas.rotate(p.roll);
    canvas.scale(p.scaleX, p.scaleY);
    final pose = visualState;
    if (pose == AvatarPose.boost ||
        pose == AvatarPose.rewind ||
        pose == AvatarPose.timeShift) {
      final direction = pose == AvatarPose.rewind ? -1.0 : 1.0;
      _ghostPaint.colorFilter = ColorFilter.mode(
        pose == AvatarPose.timeShift
            ? const Color(0xFF9CF3FF)
            : pose == AvatarPose.rewind
            ? const Color(0xFFD6B8FF)
            : const Color(0xFFFFF2A8),
        BlendMode.modulate,
      );
      for (var i = 3; i >= 1; i--) {
        canvas.save();
        canvas.translate(direction * i * w * .05, i * h * .045);
        body(_ghostPaint, .16 / i);
        canvas.restore();
      }
    }
    body(_bodyPaint, 1);
    canvas.restore();
  }

  void _renderDust(Canvas canvas, double w, double groundY) {
    final mote = SoftSprites.mote;
    if (mote == null) return;
    final color = switch (session?.era.current) {
      EraType.cyber => const Color(0xFF8FF6FF),
      EraType.modern => const Color(0xFFCFCBC4),
      _ => const Color(0xFFC9A57E),
    };
    _dustPaint.colorFilter = ColorFilter.mode(color, BlendMode.srcIn);
    for (final d in _dust) {
      if (!d.alive) continue;
      final t = d.age / d.life;
      final r = d.size * (1 + t * 2.2);
      _dustPaint.color = Color.fromRGBO(0, 0, 0, (1 - t) * .42);
      canvas.drawImageRect(
        mote,
        SoftSprites.moteRect,
        Rect.fromCenter(
          center: Offset(w / 2 + d.x, groundY + d.y - r * .3),
          width: r * 2,
          height: r * 1.4,
        ),
        _dustPaint,
      );
    }
  }
}
