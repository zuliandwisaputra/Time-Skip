import 'dart:math' as math;
import 'package:flutter/material.dart';

class TemporalMark extends StatelessWidget {
  const TemporalMark({this.size = 76, super.key});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Time Skip temporal portal',
    image: true,
    child: CustomPaint(size: Size.square(size), painter: const _MarkPainter()),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero), r = size.width * .36;
    final rect = Rect.fromCircle(center: center, radius: r);
    canvas.drawCircle(
      center,
      r * 1.3,
      Paint()
        ..shader = RadialGradient(
          colors: const [Color(0x556BE9DD), Color(0x006BE9DD)],
        ).createShader(rect.inflate(r * .3)),
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(
        rect,
        -math.pi * .6 + i * 2.1,
        1.65,
        false,
        Paint()
          ..color = [
            const Color(0xFF72F2DE),
            const Color(0xFF82ABFF),
            const Color(0xFFCAAEFF),
          ][i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * .09
          ..strokeCap = StrokeCap.round,
      );
    }
    final arrow = Path()
      ..moveTo(center.dx - r * .2, center.dy - r * .5)
      ..lineTo(center.dx + r * .4, center.dy)
      ..lineTo(center.dx - r * .2, center.dy + r * .5);
    canvas.drawPath(
      arrow,
      Paint()
        ..color = const Color(0xFFF4FCFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * .075
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
