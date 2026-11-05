import '../polish/visual_quality.dart';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flame/components.dart';
import '../systems/runner_session.dart';
import '../world/runner_projection.dart';

/// Fixed draw count, no per-frame entities. All animation uses simulation clocks.
class PowerUpEffectComponent extends Component with HasGameReference {
  PowerUpEffectComponent(this.session, {this.visuals = const VisualQuality()})
    : super(priority: 32);
  final RunnerSession session;
  final VisualQuality visuals;
  int _energyCount = 0;
  double energyPulse = 0;
  @override
  void update(double dt) {
    super.update(dt);
    if (session.energyPickups.totalCollected > _energyCount) energyPulse = .45;
    if (session.energyPickups.totalCollected < _energyCount) energyPulse = 0;
    _energyCount = session.energyPickups.totalCollected;
    energyPulse = math.max(0, energyPulse - dt);
  }

  void _paintEnergy(Canvas canvas, Offset start) {
    if (energyPulse <= 0) return;
    final t = 1 - energyPulse / .45,
        end = Offset(game.size.x * .45, 62),
        point = Offset.lerp(start, end, t * t)!;
    canvas.drawCircle(
      point,
      4 * (1 - t) + 2,
      Paint()..color = const Color(0xFFFFD276).withValues(alpha: 1 - t),
    );
    canvas.drawLine(
      point,
      Offset.lerp(start, end, math.max(0, t * t - .1))!,
      Paint()
        ..color = const Color(0x99FFD276)
        ..strokeWidth = 2,
    );
  }

  @override
  void render(Canvas canvas) {
    final p = RunnerProjection(
      Size(game.size.x, game.size.y),
      laneWidth: session.movement.config.laneWidth,
    );
    final ground = p.project(
      session.movement.lanePosition,
      RunnerProjection.playerDepth,
    );
    final center =
        ground -
        Offset(
          0,
          (session.movement.elevation + .7) *
              p.verticalAtDepth(RunnerProjection.playerDepth),
        );
    final t = session.timeAlive;
    _paintEnergy(canvas, center);
    if (session.powerUps.magnetActive) {
      for (final shard
          in session.collectibles.shards
              .where((s) => s.attractedLane != null)
              .take(visuals.particles)) {
        final depth = p.obstacleDepth(
              shard.distanceAhead,
              session.config.spawnDistance,
            ),
            point = p.project(shard.visualLane, depth);
        final curve = Path()
          ..moveTo(center.dx, center.dy)
          ..quadraticBezierTo(
            point.dx,
            center.dy - p.playerUnit,
            point.dx,
            point.dy - shard.elevation * p.verticalAtDepth(depth),
          );
        canvas.drawPath(
          curve,
          Paint()
            ..color = const Color(0x5564EBF7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      }

      canvas.drawOval(
        Rect.fromCenter(
          center: ground,
          width: p.playerUnit * 2.6,
          height: p.playerUnit * .75,
        ),
        Paint()
          ..color = const Color(0xAA64EBF7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      for (var i = 0; i < visuals.particles; i++) {
        final a = t * 2 + i * math.pi * 2 / visuals.particles;
        canvas.drawCircle(
          center + Offset(math.cos(a), math.sin(a)) * p.playerUnit,
          2,
          Paint()..color = const Color(0xFF64EBF7),
        );
      }
    }
    if (session.powerUps.boostActive) {
      for (final o
          in session.obstacles
              .where((o) => o.distanceAhead.abs() < 3)
              .take(visuals.particles)) {
        final depth = p.obstacleDepth(
              o.distanceAhead,
              session.config.spawnDistance,
            ),
            at = p.project(o.visualLane, depth) - Offset(0, p.playerUnit * .5);
        final fade = 1 - o.distanceAhead.abs() / 3;
        for (var ray = 0; ray < 3; ray++) {
          final a = (ray - 1) * .8;
          canvas.drawLine(
            at + Offset(a * p.playerUnit, -p.playerUnit * .3),
            at + Offset((a + .3) * p.playerUnit, p.playerUnit * .3),
            Paint()
              ..color = const Color(0xFFFFEEA5).withValues(alpha: fade * .7)
              ..strokeWidth = 2,
          );
        }
      }

      for (var i = 0; i < visuals.particles; i++) {
        final x = center.dx + (i - 2.5) * p.playerUnit * .18;
        canvas.drawLine(
          Offset(x, center.dy + p.playerUnit * .5),
          Offset(
            x,
            center.dy + p.playerUnit * (1.4 + .3 * math.sin(t * 12 + i)),
          ),
          Paint()
            ..color = const Color(0x66FFF2A0)
            ..strokeWidth = 3,
        );
        final side = i.isEven ? .08 : .92;
        final y = (t * 340 * visuals.motion + i * 137) % game.size.y;
        canvas.drawLine(
          Offset(game.size.x * side, y),
          Offset(game.size.x * side, y + 32),
          Paint()
            ..color = const Color(0x55FFF2A0)
            ..strokeWidth = 2,
        );
      }
    }
    final strength = session.rewind.strength;
    if (strength > 0) {
      canvas.drawRect(
        Offset.zero & Size(game.size.x, game.size.y),
        Paint()..color = Color.fromRGBO(140, 100, 240, strength * .22),
      );
      for (var i = 1; i <= (visuals.particles / 2).ceil(); i++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: center + Offset(0, -i * 18 * (1 - strength)),
              width: p.playerUnit * .6,
              height: p.playerUnit * 1.4,
            ),
            const Radius.circular(8),
          ),
          Paint()..color = Color.fromRGBO(190, 150, 255, strength * .15),
        );
        final y = (1 - strength) * game.size.y + i * 45;
        canvas.drawLine(
          Offset(game.size.x * .15, y),
          Offset(game.size.x * .05, y - 30),
          Paint()
            ..color = Color.fromRGBO(220, 190, 255, strength)
            ..strokeWidth = 2,
        );
      }
    }
  }
}
