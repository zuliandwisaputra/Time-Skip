import '../game/rendering/character_art.dart';
import '../game/rendering/phase_a_art.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/character_config.dart';
import '../../presentation/runner_avatar.dart';

class CharacterPreview extends StatelessWidget {
  const CharacterPreview({
    required this.character,
    this.height = 180,
    this.motion = true,
    super.key,
  });
  final CharacterConfig character;
  final double height;
  final bool motion;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '${character.name} character preview',
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: TweenAnimationBuilder<double>(
        key: ValueKey(character.id),
        tween: Tween(begin: 0, end: math.pi * 2),
        duration: Duration(
          milliseconds: motion && !MediaQuery.disableAnimationsOf(context)
              ? 1600
              : 0,
        ),
        builder: (context, value, _) => FutureBuilder<void>(
          future: _artReady,
          builder: (context, snapshot) =>
              CustomPaint(painter: _PreviewPainter(character, value)),
        ),
      ),
    ),
  );
}

/// Seed atlas plus the shared front poses of the derived runners.
final Future<void> _artReady = Future.wait([
  PhaseAArt.load(),
  CharacterArt.loadFronts(),
]);

bool _hasArt(String id) =>
    PhaseAArt.ready &&
    (id == 'kai' ||
        id == 'salsa' ||
        (CharacterArt.isDerived(id) && CharacterArt.fronts != null));

class _PreviewPainter extends CustomPainter {
  _PreviewPainter(this.character, this.phase)
    : artReady = _hasArt(character.id);
  final bool artReady;
  final CharacterConfig character;
  final double phase;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2),
        r = size.height * .4;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [character.accent.withValues(alpha: .25), Colors.transparent],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(
        Rect.fromCenter(center: center, width: r * 2.2, height: r * 1.8),
        i * 2.1 + phase * .08,
        1.7,
        false,
        Paint()
          ..color = character.accent.withValues(alpha: .3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, size.height * .91),
        width: r * 1.3,
        height: 10,
      ),
      Paint()..color = character.accent.withValues(alpha: .25),
    );
    canvas.save();
    canvas.translate(center.dx - size.height * .22, size.height * .08);
    if (_hasArt(character.id)) {
      canvas.translate(-size.height * .18, -size.height * .03);
      PhaseAArt.character(
        canvas,
        Rect.fromLTWH(0, 0, size.height * .82, size.height * .82),
        character.id,
        7,
      );
    } else {
      RunnerAvatar.paint(
        canvas,
        Size(size.height * .44, size.height * .82),
        character,
        phase: phase,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PreviewPainter old) =>
      old.character != character ||
      old.phase != phase ||
      old.artReady != artReady;
}
